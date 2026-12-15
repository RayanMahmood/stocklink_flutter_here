package pk.stocklink;

import androidx.room.*;

@Database(entities = LocalStore.Session.class, version = 1, exportSchema = false)
public abstract class LocalStore extends RoomDatabase {
    @Entity
    public static class Session {
        @PrimaryKey public int id = 1;
        public String token;

        public Session(String token) {
            this.token = token;
        }
    }

    @Dao
    public interface Sessions {
        @Query("SELECT token FROM Session WHERE id = 1")
        String current();

        @Insert(onConflict = OnConflictStrategy.REPLACE)
        void save(Session session);
    }

    public abstract Sessions sessions();
}